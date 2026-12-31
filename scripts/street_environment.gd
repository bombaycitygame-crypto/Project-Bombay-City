extends Node3D

# Low-cost Mumbai streetscape dressing. All props are simple meshes, grouped
# in one scene node so they can later be replaced with authored art assets.

var _street_materials: Dictionary = {}


func _ready() -> void:
	_create_central_power_network()
	_create_dharavi_power_network()
	_create_street_lights_and_trees()
	_create_traffic_markings()
	_create_tea_stalls_and_market_kiosks()
	_create_parked_two_wheelers()
	_create_bus_stops()
	_create_district_gateway_signs()
	print("Bombay City streetscape: power lines, street lights, kiosks, parked scooters, trees and district signs created.")


func _create_central_power_network() -> void:
	var previous_left := Vector3.ZERO
	var previous_right := Vector3.ZERO
	for index in range(8):
		var z := -315.0 + float(index) * 90.0
		var left := Vector3(-18.0, 0.0, z)
		var right := Vector3(18.0, 0.0, z)
		_add_utility_pole("Central_Utility_Pole_L_%02d" % index, left, 8.0)
		_add_utility_pole("Central_Utility_Pole_R_%02d" % index, right, 8.0)
		if index > 0:
			_add_wire(previous_left + Vector3(0, 7.15, 0), left + Vector3(0, 7.15, 0), Color(0.08, 0.09, 0.10))
			_add_wire(previous_right + Vector3(0, 7.15, 0), right + Vector3(0, 7.15, 0), Color(0.08, 0.09, 0.10))
		_add_wire(left + Vector3(0, 7.15, 0), right + Vector3(0, 7.15, 0), Color(0.08, 0.09, 0.10))
		previous_left = left
		previous_right = right

	var previous_top := Vector3.ZERO
	var previous_bottom := Vector3.ZERO
	for index in range(8):
		var x := -315.0 + float(index) * 90.0
		var top := Vector3(x, 0.0, -18.0)
		var bottom := Vector3(x, 0.0, 18.0)
		_add_utility_pole("Central_Utility_Pole_T_%02d" % index, top, 7.2)
		_add_utility_pole("Central_Utility_Pole_B_%02d" % index, bottom, 7.2)
		if index > 0:
			_add_wire(previous_top + Vector3(0, 6.55, 0), top + Vector3(0, 6.55, 0), Color(0.08, 0.09, 0.10))
			_add_wire(previous_bottom + Vector3(0, 6.55, 0), bottom + Vector3(0, 6.55, 0), Color(0.08, 0.09, 0.10))
		_add_wire(top + Vector3(0, 6.55, 0), bottom + Vector3(0, 6.55, 0), Color(0.08, 0.09, 0.10))
		previous_top = top
		previous_bottom = bottom


func _create_dharavi_power_network() -> void:
	# Dense low-voltage overhead lines along the narrow Dharavi lanes.
	for lane_index in range(5):
		var x := -2325.0 + float(lane_index) * 150.0
		# Keep each pole run on the verge of the north-south alley, and offset poles
		# from cross-street centre lines so they never stand in the junction.
		var previous := Vector3(x + 3.5, 0.0, -965.0)
		for pole_index in range(6):
			var z := -965.0 + float(pole_index) * 150.0
			var position := Vector3(x + 3.5, 0.0, z)
			_add_utility_pole("Dharavi_Utility_Pole_%02d_%02d" % [lane_index, pole_index], position, 6.2, true)
			if pole_index > 0:
				_add_wire(previous + Vector3(0, 5.65, 0), position + Vector3(0, 5.65, 0), Color(0.09, 0.10, 0.11))
			previous = position


func _add_utility_pole(node_name: String, position: Vector3, height: float, compact: bool = false) -> void:
	var pole := MeshInstance3D.new()
	pole.name = node_name
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.09 if compact else 0.13
	pole_mesh.bottom_radius = 0.15 if compact else 0.21
	pole_mesh.height = height
	pole_mesh.radial_segments = 7
	pole.mesh = pole_mesh
	pole.position = position + Vector3(0.0, height * 0.5, 0.0)
	pole.material_override = _material(Color(0.34, 0.29, 0.22))
	add_child(pole)

	var crossbar := MeshInstance3D.new()
	crossbar.name = node_name + "_Crossbar"
	var crossbar_mesh := BoxMesh.new()
	crossbar_mesh.size = Vector3(1.6 if compact else 2.5, 0.13, 0.16)
	crossbar.mesh = crossbar_mesh
	crossbar.position = position + Vector3(0.0, height - 0.55, 0.0)
	crossbar.material_override = _material(Color(0.27, 0.25, 0.21))
	add_child(crossbar)


func _add_wire(start: Vector3, finish: Vector3, color: Color) -> void:
	var delta := finish - start
	var length := delta.length()
	if length < 1.0:
		return
	var wire := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.045, 0.045, length)
	wire.mesh = mesh
	wire.position = (start + finish) * 0.5
	wire.rotation.y = atan2(delta.x, delta.z)
	wire.material_override = _material(color)
	add_child(wire)


func _create_traffic_markings() -> void:
	# Zebra crossings and stop bars at the first playable central junctions.
	var junctions: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(360.0, 0.0), Vector2(-360.0, 0.0),
		Vector2(0.0, 360.0), Vector2(0.0, -360.0)
	]
	for junction_index in range(junctions.size()):
		var junction := junctions[junction_index]
		for side in [-1.0, 1.0]:
			for stripe_index in range(7):
				var offset := (float(stripe_index) - 3.0) * 1.35
				_add_box(self, "Zebra_NorthSouth_%02d" % (junction_index * 20 + stripe_index), Vector3(20.0, 0.035, 0.62), Vector3(junction.x, 0.16, junction.y + side * 17.0 + offset), Color(0.86, 0.88, 0.84))
				_add_box(self, "Zebra_EastWest_%02d" % (junction_index * 20 + stripe_index), Vector3(0.62, 0.035, 20.0), Vector3(junction.x + side * 17.0 + offset, 0.16, junction.y), Color(0.86, 0.88, 0.84))
		_add_box(self, "Junction_Stop_Bar_%02d" % junction_index, Vector3(20.0, 0.035, 0.24), Vector3(junction.x, 0.16, junction.y - 23.0), Color(0.90, 0.88, 0.72))


func _create_street_lights_and_trees() -> void:
	# Warm street lamps follow the main central sidewalks.
	for index in range(7):
		var z := -270.0 + float(index) * 90.0
		_add_street_lamp(Vector3(-15.8, 0.0, z))
		_add_street_lamp(Vector3(15.8, 0.0, z + 42.0))
	for index in range(7):
		var x := -270.0 + float(index) * 90.0
		_add_street_lamp(Vector3(x, 0.0, -15.8))
		_add_street_lamp(Vector3(x + 42.0, 0.0, 15.8))

	# Tree rows and pocket greens give suburbs and the southern promenade
	# a different visual character from the dense central business streets.
	for index in range(12):
		var x := -4450.0 + float(index) * 72.0
		_add_tree(Vector3(x, 0.0, -2200.0), 0.85 + float(index % 4) * 0.08)
		_add_tree(Vector3(x + 28.0, 0.0, -2050.0), 0.90)
	for index in range(10):
		var z := 2350.0 + float(index) * 72.0
		_add_tree(Vector3(-650.0, 0.0, z), 1.0)
		_add_tree(Vector3(1600.0, 0.0, z), 0.95)
	for index in range(8):
		var x := 2700.0 + float(index) * 80.0
		_add_tree(Vector3(x, 0.0, -3850.0), 1.0)


func _add_street_lamp(position: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Mumbai_Street_Lamp"
	root.position = position
	add_child(root)
	_add_cylinder(root, "Lamp_Post", 0.10, 0.10, 6.2, Vector3(0.0, 3.1, 0.0), Color(0.20, 0.22, 0.23))
	_add_box(root, "Lamp_Arm", Vector3(1.15, 0.12, 0.12), Vector3(0.48, 6.0, 0.0), Color(0.22, 0.23, 0.23))
	_add_box(root, "Lamp_Head", Vector3(0.56, 0.20, 0.34), Vector3(0.98, 5.9, 0.0), Color(0.88, 0.76, 0.45))
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.76, 0.38)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.60, 0.22)
	glow.emission_energy_multiplier = 1.0
	var lamp_glass := MeshInstance3D.new()
	var glass_mesh := BoxMesh.new()
	glass_mesh.size = Vector3(0.42, 0.08, 0.25)
	lamp_glass.mesh = glass_mesh
	lamp_glass.position = Vector3(0.98, 5.78, 0.0)
	lamp_glass.material_override = glow
	root.add_child(lamp_glass)


func _add_tree(position: Vector3, tree_scale: float) -> void:
	var tree := Node3D.new()
	tree.name = "Mumbai_Roadside_Tree"
	tree.position = position
	tree.scale = Vector3.ONE * tree_scale
	add_child(tree)
	_add_cylinder(tree, "Tree_Trunk", 0.22, 0.30, 2.5, Vector3(0.0, 1.25, 0.0), Color(0.28, 0.17, 0.09))
	_add_sphere(tree, "Tree_Canopy_Lower", Vector3(0.0, 3.2, 0.0), Vector3(2.7, 2.0, 2.7), Color(0.12, 0.35, 0.16))
	_add_sphere(tree, "Tree_Canopy_Upper", Vector3(0.35, 4.25, 0.18), Vector3(2.0, 1.7, 2.0), Color(0.17, 0.42, 0.20))


func _create_tea_stalls_and_market_kiosks() -> void:
	_add_tea_stall("Central_Chai_Stall", Vector3(12.4, 0.0, -60.0), "CUTTING CHAI", Color(0.76, 0.43, 0.15))
	_add_tea_stall("Central_Vada_Pav_Stall", Vector3(-12.4, 0.0, 65.0), "VADA PAV", Color(0.68, 0.18, 0.10))
	_add_tea_stall("Dharavi_Tea_Kiosk", Vector3(-1800.0, 0.0, -1045.0), "CHAI", Color(0.08, 0.30, 0.62))
	_add_tea_stall("Dharavi_Fruit_Kiosk", Vector3(-1700.0, 0.0, 45.0), "FRUIT", Color(0.18, 0.43, 0.22))
	_add_tea_stall("South_Mumbai_Cafe_Cart", Vector3(257.4, 0.0, 2180.0), "IRANI CAFE", Color(0.48, 0.30, 0.18))
	_add_tea_stall("Navi_Mumbai_Food_Cart", Vector3(4442.4, 0.0, -2670.0), "STREET FOOD", Color(0.16, 0.39, 0.50))


func _add_tea_stall(node_name: String, position: Vector3, sign_text: String, accent: Color) -> void:
	var stall := Node3D.new()
	stall.name = node_name
	stall.position = position
	add_child(stall)
	_add_box(stall, "Food_Counter", Vector3(2.2, 1.05, 1.25), Vector3(0.0, 0.55, 0.0), Color(0.35, 0.28, 0.21))
	_add_box(stall, "Counter_Top", Vector3(2.45, 0.15, 1.45), Vector3(0.0, 1.15, 0.0), Color(0.66, 0.62, 0.53))
	_add_box(stall, "Awning", Vector3(2.65, 0.20, 2.0), Vector3(0.0, 2.35, 0.0), accent)
	for side in [-1.0, 1.0]:
		_add_cylinder(stall, "Awning_Support", 0.065, 0.065, 1.35, Vector3(side * 1.15, 1.68, 0.0), Color(0.24, 0.23, 0.20))
	_add_box(stall, "Menu_Board", Vector3(2.0, 0.52, 0.10), Vector3(0.0, 1.78, -0.75), Color(0.10, 0.12, 0.11))
	_add_label(stall, sign_text, Vector3(0.0, 1.77, -0.68), accent, 34)


func _create_parked_two_wheelers() -> void:
	var positions: Array[Vector3] = [
		Vector3(12.4, 0.0, -115.0), Vector3(12.4, 0.0, -95.0),
		Vector3(-12.4, 0.0, 112.0), Vector3(-12.4, 0.0, 132.0),
		Vector3(112.0, 0.0, 12.4), Vector3(-112.0, 0.0, -12.4),
		Vector3(-2440.0, 0.0, -940.0), Vector3(-1160.0, 0.0, -120.0),
		Vector3(257.4, 0.0, 2230.0), Vector3(4442.4, 0.0, -2630.0)
	]
	var colors: Array[Color] = [
		Color(0.72, 0.14, 0.10), Color(0.08, 0.20, 0.64),
		Color(0.82, 0.79, 0.67), Color(0.14, 0.15, 0.16)
	]
	for index in range(positions.size()):
		_add_parked_scooter("Parked_Scooter_%02d" % index, positions[index], colors[index % colors.size()], index % 2 == 0, index >= 4 && index <= 5)


func _add_parked_scooter(node_name: String, position: Vector3, body_color: Color, scooter: bool, horizontal: bool = false) -> void:
	var bike := Node3D.new()
	bike.name = node_name
	bike.position = position
	bike.rotation.y = PI * 0.5 if horizontal else 0.0
	add_child(bike)
	_add_cylinder(bike, "Front_Wheel", 0.34, 0.34, 0.16, Vector3(0.0, 0.36, 0.88), Color(0.035, 0.04, 0.045), true)
	_add_cylinder(bike, "Rear_Wheel", 0.34, 0.34, 0.16, Vector3(0.0, 0.36, -0.82), Color(0.035, 0.04, 0.045), true)
	_add_box(bike, "Two_Wheeler_Body", Vector3(0.56, 0.48, 1.25), Vector3(0.0, 0.72, 0.0), body_color)
	_add_box(bike, "Seat", Vector3(0.48, 0.16, 0.70), Vector3(0.0, 1.05, -0.28), Color(0.10, 0.10, 0.11))
	if scooter:
		_add_box(bike, "Scooter_Front_Shield", Vector3(0.62, 0.76, 0.18), Vector3(0.0, 1.0, 0.65), body_color)
	else:
		_add_box(bike, "Motorcycle_Tank", Vector3(0.58, 0.48, 0.56), Vector3(0.0, 1.14, 0.18), body_color)
	_add_box(bike, "Handlebar", Vector3(1.05, 0.08, 0.10), Vector3(0.0, 1.38, 0.70), Color(0.15, 0.16, 0.16))


func _create_bus_stops() -> void:
	_add_bus_stop("Central_Bus_Stop", Vector3(12.8, 0.0, -260.0))
	_add_bus_stop("South_Bus_Stop", Vector3(257.4, 0.0, 2440.0))
	_add_bus_stop("Navi_Bus_Stop", Vector3(4442.4, 0.0, -2450.0))


func _add_bus_stop(node_name: String, position: Vector3) -> void:
	var shelter := Node3D.new()
	shelter.name = node_name
	shelter.position = position
	add_child(shelter)
	_add_box(shelter, "Shelter_Base", Vector3(3.5, 0.18, 2.0), Vector3(0.0, 0.10, 0.0), Color(0.42, 0.43, 0.41))
	_add_box(shelter, "Shelter_Roof", Vector3(3.7, 0.22, 2.2), Vector3(0.0, 2.65, 0.0), Color(0.13, 0.30, 0.42))
	for side in [-1.0, 1.0]:
		_add_cylinder(shelter, "Shelter_Pillar", 0.09, 0.09, 2.5, Vector3(side * 1.55, 1.35, 0.0), Color(0.68, 0.69, 0.66))
	_add_label(shelter, "BUS STOP", Vector3(0.0, 2.15, 0.0), Color(0.95, 0.84, 0.38), 26)


func _create_district_gateway_signs() -> void:
	_add_district_sign("WEST MUMBAI", Vector3(-4300.0, 0.0, -1940.0), Color(0.70, 0.34, 0.25))
	_add_district_sign("NORTH MUMBAI", Vector3(-3800.0, 0.0, -2630.0), Color(0.24, 0.47, 0.32))
	_add_district_sign("FILM CITY", Vector3(-2000.0, 0.0, -2640.0), Color(0.40, 0.28, 0.53))
	_add_district_sign("DHARAVI", Vector3(-1800.0, 0.0, -1030.0), Color(0.08, 0.30, 0.64))
	_add_district_sign("CENTRAL MUMBAI", Vector3(0.0, 0.0, -830.0), Color(0.44, 0.38, 0.28))
	_add_district_sign("SOUTH MUMBAI", Vector3(300.0, 0.0, 2220.0), Color(0.59, 0.43, 0.29))
	_add_district_sign("EAST MUMBAI", Vector3(3700.0, 0.0, -1020.0), Color(0.43, 0.43, 0.36))
	_add_district_sign("NAVI MUMBAI", Vector3(4500.0, 0.0, -2680.0), Color(0.20, 0.43, 0.52))
	_add_district_sign("THANE EXTENSION", Vector3(3100.0, 0.0, -3770.0), Color(0.29, 0.48, 0.35))


func _add_district_sign(sign_text: String, position: Vector3, accent: Color) -> void:
	var sign_root := Node3D.new()
	sign_root.name = sign_text.replace(" ", "_") + "_District_Gateway"
	sign_root.position = position
	add_child(sign_root)
	_add_cylinder(sign_root, "Sign_Post_Left", 0.16, 0.16, 4.2, Vector3(-5.0, 2.1, 0.0), Color(0.28, 0.29, 0.28))
	_add_cylinder(sign_root, "Sign_Post_Right", 0.16, 0.16, 4.2, Vector3(5.0, 2.1, 0.0), Color(0.28, 0.29, 0.28))
	_add_box(sign_root, "District_Sign_Board", Vector3(11.0, 2.3, 0.34), Vector3(0.0, 4.0, 0.0), accent)
	_add_label(sign_root, sign_text, Vector3(0.0, 3.7, 0.22), Color(1.0, 0.97, 0.87), 40)


func _add_label(parent: Node3D, label_text: String, position: Vector3, color: Color, text_size: int) -> void:
	var label := Label3D.new()
	label.text = label_text
	label.position = position
	label.font_size = text_size
	label.pixel_size = 0.012
	label.modulate = color
	label.outline_size = 5
	label.outline_modulate = Color(0.025, 0.035, 0.045, 1.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)


func _add_box(parent: Node3D, node_name: String, dimensions: Vector3, position: Vector3, color: Color) -> void:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.position = position
	visual.material_override = _material(color)
	parent.add_child(visual)


func _add_cylinder(parent: Node3D, node_name: String, top_radius: float, bottom_radius: float, height: float, position: Vector3, color: Color, rotate_wheel: bool = false) -> void:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 8
	visual.mesh = mesh
	visual.position = position
	if rotate_wheel:
		visual.rotation.z = PI * 0.5
	visual.material_override = _material(color)
	parent.add_child(visual)


func _add_sphere(parent: Node3D, node_name: String, position: Vector3, dimensions: Vector3, color: Color) -> void:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	visual.mesh = mesh
	visual.position = position
	visual.scale = dimensions * 0.5
	visual.material_override = _material(color)
	parent.add_child(visual)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	return material
