
extends Node3D

const REGISTRY_PATH := "res://sector_registry.json"
const ROAD_SPACING := 600.0

const BLOCK_CENTRES := [
    -900.0, -300.0, 300.0, 900.0
]

func _ready() -> void:
    build_world()


func build_world() -> void:
    var registry := load_sector_registry()

    if registry.is_empty():
        push_error("Bombay City: sector_registry.json could not be loaded.")
        return

    var dimensions: Array = registry.get(
        "sector_dimensions", [6000, 2000, 6000]
    )

    if dimensions.size() < 3:
        push_error("Bombay City: invalid sector dimensions.")
        return

    var sector_size := Vector3(
        float(dimensions[0]),
        0.0,
        float(dimensions[2])
    )

    var sectors: Array = registry.get("sectors", [])
    var central_sector: Node3D = null

    for sector_data in sectors:
        if typeof(sector_data) != TYPE_DICTIONARY:
            continue

        var sector: Dictionary = sector_data
        var sector_root := create_sector(sector, sector_size)

        if str(sector.get("id", "")) == "central_mumbai":
            central_sector = sector_root

    if central_sector != null:
        create_central_neighbourhood(central_sector)
    else:
        push_warning("Central Mumbai sector was not found.")

    print("Bombay City: world blockout generated.")


func load_sector_registry() -> Dictionary:
    if not FileAccess.file_exists(REGISTRY_PATH):
        push_error("Missing file: " + REGISTRY_PATH)
        return {}

    var file := FileAccess.open(REGISTRY_PATH, FileAccess.READ)

    if file == null:
        push_error("Could not open sector registry.")
        return {}

    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()

    if typeof(parsed) != TYPE_DICTIONARY:
        push_error("Sector registry contains invalid JSON.")
        return {}

    return parsed


func create_sector(
    sector: Dictionary,
    sector_size: Vector3
) -> Node3D:

    var sector_id := str(sector.get("id", "unknown"))
    var sector_position: Array = sector.get(
        "position", [0, 0, 0]
    )

    if sector_position.size() < 3:
        push_warning("Invalid sector position: " + sector_id)
        return null

    var sector_root := Node3D.new()
    sector_root.name = "Sector_" + sector_id
    sector_root.position = Vector3(
        float(sector_position[0]),
        float(sector_position[1]),
        float(sector_position[2])
    )
    add_child(sector_root)

    create_sector_ground(sector_root, sector_size, sector_id)
    create_sector_roads(sector_root, sector_size)

    return sector_root


func create_sector_ground(
    parent: Node3D,
    sector_size: Vector3,
    sector_id: String
) -> void:

    var ground_size := Vector3(
        sector_size.x, 2.0, sector_size.z
    )

    var ground_body := StaticBody3D.new()
    ground_body.name = "GroundCollision"
    parent.add_child(ground_body)

    var ground_shape := CollisionShape3D.new()
    var collision_box := BoxShape3D.new()
    collision_box.size = ground_size
    ground_shape.shape = collision_box
    ground_shape.position = Vector3(0, -1, 0)
    ground_body.add_child(ground_shape)

    var ground_mesh := BoxMesh.new()
    ground_mesh.size = ground_size

    var ground_visual := MeshInstance3D.new()
    ground_visual.name = "GroundVisual"
    ground_visual.mesh = ground_mesh
    ground_visual.position = Vector3(0, -1, 0)
    ground_visual.material_override = make_material(
        sector_ground_color(sector_id)
    )
    parent.add_child(ground_visual)


func sector_ground_color(sector_id: String) -> Color:
    if sector_id == "nature_coastal":
        return Color(0.24, 0.39, 0.25)

    if sector_id == "coastal_zone":
        return Color(0.25, 0.38, 0.39)

    if sector_id == "airport_industrial":
        return Color(0.34, 0.34, 0.32)

    return Color(0.34, 0.40, 0.31)


func create_sector_roads(
    parent: Node3D,
    sector_size: Vector3
) -> void:

    var road_count := int(round(
        sector_size.x / ROAD_SPACING
    ))

    for index in range(road_count + 1):
        var offset := (
            -sector_size.x * 0.5
            + float(index) * ROAD_SPACING
        )

        var road_width := 10.0

        if index == int(road_count / 2):
            road_width = 24.0

        add_visual_box(
            parent,
            "Road_East_West",
            Vector3(sector_size.x, 0.12, road_width),
            Vector3(0, 0.07, offset),
            Color(0.12, 0.13, 0.14)
        )

        add_visual_box(
            parent,
            "Road_North_South",
            Vector3(road_width, 0.12, sector_size.z),
            Vector3(offset, 0.07, 0),
            Color(0.12, 0.13, 0.14)
        )


func create_central_neighbourhood(parent: Node3D) -> void:
    var house_number := 0

    for block_x in BLOCK_CENTRES:
        for block_z in BLOCK_CENTRES:
            for row in range(3):
                for column in range(3):
                    var local_position := Vector3(
                        block_x + float(column - 1) * 34.0,
                        0.0,
                        block_z + float(row - 1) * 34.0
                    )

                    create_indian_house(
                        parent, local_position, house_number
                    )

                    house_number += 1

    print("Central Mumbai: %d houses created." % house_number)


func create_indian_house(
    parent: Node3D,
    local_position: Vector3,
    house_number: int
) -> void:

    var palette := [
        Color(0.80, 0.65, 0.48),
        Color(0.88, 0.76, 0.58),
        Color(0.68, 0.76, 0.70),
        Color(0.77, 0.69, 0.57),
        Color(0.86, 0.79, 0.65)
    ]

    var wall_color: Color = palette[
        house_number % palette.size()
    ]

    var width := 22.0 + float(house_number % 3) * 3.0
    var depth := 18.0 + float(house_number % 2) * 3.0
    var height := 8.0 + float(house_number % 4) * 1.5

    var house := StaticBody3D.new()
    house.name = "Indian_House_%03d" % house_number
    house.position = local_position
    parent.add_child(house)

    var body_size := Vector3(width, height, depth)

    var house_shape := BoxShape3D.new()
    house_shape.size = body_size

    var collision := CollisionShape3D.new()
    collision.shape = house_shape
    collision.position = Vector3(0, height * 0.5, 0)
    house.add_child(collision)

    var wall_mesh := BoxMesh.new()
    wall_mesh.size = body_size

    var wall_visual := MeshInstance3D.new()
    wall_visual.mesh = wall_mesh
    wall_visual.position = Vector3(0, height * 0.5, 0)
    wall_visual.material_override = make_material(wall_color)
    house.add_child(wall_visual)

    add_visual_box(
        house,
        "Flat_Roof",
        Vector3(width + 1, 0.5, depth + 1),
        Vector3(0, height + 0.25, 0),
        Color(0.32, 0.30, 0.27)
    )

    add_visual_box(
        house,
        "Front_Door",
        Vector3(2.0, 2.7, 0.15),
        Vector3(0, 1.35, depth * 0.5 + 0.08),
        Color(0.25, 0.14, 0.08)
    )

    for side in [-1.0, 1.0]:
        add_visual_box(
            house,
            "Front_Window",
            Vector3(2.5, 1.8, 0.15),
            Vector3(
                side * width * 0.25,
                height * 0.58,
                depth * 0.5 + 0.08
            ),
            Color(0.18, 0.42, 0.54)
        )


func add_visual_box(
    parent: Node3D,
    label: String,
    dimensions: Vector3,
    local_position: Vector3,
    color: Color
) -> MeshInstance3D:

    var visual := MeshInstance3D.new()
    visual.name = label

    var box := BoxMesh.new()
    box.size = dimensions

    visual.mesh = box
    visual.position = local_position
    visual.material_override = make_material(color)

    parent.add_child(visual)
    return visual


func make_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.9
    return material
    
