
extends Node3D

const REGISTRY_PATH := "res://sector_registry.json"
const ROAD_SPACING := 600.0

const BLOCK_CENTRES := [
    -900.0, -300.0, 300.0, 900.0
]

# Reuse materials instead of creating duplicates for every mesh.
var material_cache: Dictionary = {}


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

        if sector_root == null:
            continue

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

    create_sector_ground(
        sector_root,
        sector_size,
        sector_id
    )

    create_sector_roads(
        sector_root,
        sector_size
    )

    return sector_root


func create_sector_ground(
    parent: Node3D,
    sector_size: Vector3,
    sector_id: String
) -> void:

    var ground_size := Vector3(
        sector_size.x,
        2.0,
        sector_size.z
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
                        parent,
                        local_position,
                        house_number
                    )

                    house_number += 1

    print(
        "Central Mumbai: %d houses created." % house_number
    )


# --------------------------------------------------
# INDIAN HOUSE GENERATOR
# --------------------------------------------------

func create_indian_house(
    parent: Node3D,
    local_position: Vector3,
    house_number: int
) -> void:

    var palette: Array[Color] = [
        Color(0.80, 0.65, 0.48),
        Color(0.88, 0.76, 0.58),
        Color(0.68, 0.76, 0.70),
        Color(0.77, 0.69, 0.57),
        Color(0.86, 0.79, 0.65),
        Color(0.72, 0.57, 0.48),
        Color(0.65, 0.72, 0.76)
    ]

    var wall_color: Color = palette[
        house_number % palette.size()
    ]

    var width := 22.0 + float(house_number % 3) * 3.0
    var depth := 18.0 + float(house_number % 2) * 3.0

    var floor_count: int = 1 + (house_number % 3)
    var floor_height := 3.2
    var height := float(floor_count) * floor_height

    var front_z := depth * 0.5 + 0.08

    var trim_color := Color(0.91, 0.83, 0.70)
    var roof_color := Color(0.32, 0.30, 0.27)
    var glass_color := Color(0.15, 0.38, 0.48)

    var house := StaticBody3D.new()
    house.name = "Indian_House_%03d" % house_number
    house.position = local_position
    parent.add_child(house)

    # Main building collision.
    var body_size := Vector3(width, height, depth)

    add_box_collision(
        house,
        body_size,
        Vector3(0, height * 0.5, 0)
    )

    # Main building walls.
    add_visual_box(
        house,
        "Main_Walls",
        body_size,
        Vector3(0, height * 0.5, 0),
        wall_color
    )

    # Front entrance door.
    add_visual_box(
        house,
        "Front_Door",
        Vector3(2.2, 2.5, 0.15),
        Vector3(0, 1.25, front_z),
        Color(0.25, 0.14, 0.08)
    )

    # Door frame.
    add_visual_box(
        house,
        "Door_Frame_Left",
        Vector3(0.14, 2.75, 0.20),
        Vector3(-1.17, 1.37, front_z + 0.04),
        trim_color
    )

    add_visual_box(
        house,
        "Door_Frame_Right",
        Vector3(0.14, 2.75, 0.20),
        Vector3(1.17, 1.37, front_z + 0.04),
        trim_color
    )

    add_visual_box(
        house,
        "Door_Frame_Top",
        Vector3(2.48, 0.14, 0.20),
        Vector3(0, 2.74, front_z + 0.04),
        trim_color
    )

    # Windows on every floor.
    for floor_index in range(floor_count):
        var floor_y := float(floor_index) * floor_height

        if floor_index > 0:
            add_visual_box(
                house,
                "Front_Floor_Band",
                Vector3(width + 0.35, 0.16, 0.24),
                Vector3(0, floor_y, front_z + 0.02),
                trim_color
            )

        var window_y := floor_y + 1.9

        add_front_window(
            house,
            "Front_Window_Left_%d" % floor_index,
            -width * 0.25,
            window_y,
            front_z,
            glass_color,
            trim_color
        )

        add_front_window(
            house,
            "Front_Window_Right_%d" % floor_index,
            width * 0.25,
            window_y,
            front_z,
            glass_color,
            trim_color
        )

        # Small side windows.
        if floor_index > 0:
            add_visual_box(
                house,
                "Side_Window_Left",
                Vector3(0.14, 1.4, 2.0),
                Vector3(
                    -width * 0.5 - 0.07,
                    window_y,
                    0
                ),
                glass_color
            )

            add_visual_box(
                house,
                "Side_Window_Right",
                Vector3(0.14, 1.4, 2.0),
                Vector3(
                    width * 0.5 + 0.07,
                    window_y,
                    0
                ),
                glass_color
            )

    # Balconies on selected two- and three-storey buildings.
    if floor_count >= 2 and house_number % 2 == 0:
        create_house_balcony(
            house,
            width,
            depth,
            floor_height,
            trim_color
        )

    # Roof slab with collision.
    var roof_size := Vector3(
        width + 1.0,
        0.30,
        depth + 1.0
    )

    add_visual_box(
        house,
        "Flat_Roof",
        roof_size,
        Vector3(0, height + 0.15, 0),
        roof_color
    )

    add_box_collision(
        house,
        roof_size,
        Vector3(0, height + 0.15, 0)
    )

    # Roof parapet walls.
    var parapet_y := height + 0.72

    add_visual_box(
        house,
        "Roof_Front_Parapet",
        Vector3(width + 1.0, 0.85, 0.20),
        Vector3(0, parapet_y, depth * 0.5),
        trim_color
    )

    add_visual_box(
        house,
        "Roof_Back_Parapet",
        Vector3(width + 1.0, 0.85, 0.20),
        Vector3(0, parapet_y, -depth * 0.5),
        trim_color
    )

    add_visual_box(
        house,
        "Roof_Left_Parapet",
        Vector3(0.20, 0.85, depth),
        Vector3(-width * 0.5, parapet_y, 0),
        trim_color
    )

    add_visual_box(
        house,
        "Roof_Right_Parapet",
        Vector3(0.20, 0.85, depth),
        Vector3(width * 0.5, parapet_y, 0),
        trim_color
    )

    # Rooftop water tanks on selected houses.
    if house_number % 4 == 0:
        add_visual_box(
            house,
            "Rooftop_Water_Tank",
            Vector3(2.8, 2.4, 2.8),
            Vector3(
                width * 0.20,
                height + 1.65,
                -depth * 0.15
            ),
            Color(0.18, 0.25, 0.32)
        )

        add_visual_box(
            house,
            "Water_Tank_Base",
            Vector3(3.0, 0.25, 3.0),
            Vector3(
                width * 0.20,
                height + 0.45,
                -depth * 0.15
            ),
            Color(0.45, 0.45, 0.42)
        )


# --------------------------------------------------
# WINDOW DETAILS
# --------------------------------------------------

func add_front_window(
    parent: Node3D,
    window_name: String,
    center_x: float,
    center_y: float,
    front_z: float,
    glass_color: Color,
    frame_color: Color
) -> void:

    # Outer window frame.
    add_visual_box(
        parent,
        window_name + "_Frame",
        Vector3(2.85, 1.90, 0.16),
        Vector3(center_x, center_y, front_z + 0.05),
        frame_color
    )

    # Glass panel.
    add_visual_box(
        parent,
        window_name + "_Glass",
        Vector3(2.55, 1.60, 0.08),
        Vector3(center_x, center_y, front_z + 0.15),
        glass_color
    )

    # Vertical window divider.
    add_visual_box(
        parent,
        window_name + "_Divider",
        Vector3(0.08, 1.60, 0.10),
        Vector3(center_x, center_y, front_z + 0.21),
        frame_color
    )


# --------------------------------------------------
# BALCONY GENERATOR
# --------------------------------------------------

func create_house_balcony(
    house: StaticBody3D,
    width: float,
    depth: float,
    floor_height: float,
    trim_color: Color
) -> void:

    var balcony_width := width * 0.58
    var balcony_depth := 1.25
    var balcony_z := depth * 0.5 + 0.62
    var balcony_y := floor_height + 0.10

    # Balcony floor.
    var balcony_floor := Vector3(
        balcony_width,
        0.20,
        balcony_depth
    )

    add_visual_box(
        house,
        "Balcony_Floor",
        balcony_floor,
        Vector3(0, balcony_y, balcony_z),
        trim_color
    )

    # Balcony floor collision.
    add_box_collision(
        house,
        balcony_floor,
        Vector3(0, balcony_y, balcony_z)
    )

    # Front railing.
    add_visual_box(
        house,
        "Balcony_Front_Railing",
        Vector3(balcony_width, 0.75, 0.14),
        Vector3(
            0,
            balcony_y + 0.48,
            balcony_z + balcony_depth * 0.5
        ),
        Color(0.22, 0.25, 0.27)
    )

    # Left balcony railing.
    add_visual_box(
        house,
        "Balcony_Left_Railing",
        Vector3(0.14, 0.75, balcony_depth),
        Vector3(
            -balcony_width * 0.5,
            balcony_y + 0.48,
            balcony_z
        ),
        Color(0.22, 0.25, 0.27)
    )

    # Right balcony railing.
    add_visual_box(
        house,
        "Balcony_Right_Railing",
        Vector3(0.14, 0.75, balcony_depth),
        Vector3(
            balcony_width * 0.5,
            balcony_y + 0.48,
            balcony_z
        ),
        Color(0.22, 0.25, 0.27)
    )


# --------------------------------------------------
# COLLISION HELPER
# --------------------------------------------------

func add_box_collision(
    parent: StaticBody3D,
    dimensions: Vector3,
    local_position: Vector3
) -> CollisionShape3D:

    var collision := CollisionShape3D.new()
    collision.name = "BoxCollision"

    var shape := BoxShape3D.new()
    shape.size = dimensions

    collision.shape = shape
    collision.position = local_position

    parent.add_child(collision)

    return collision


# --------------------------------------------------
# VISUAL BOX HELPER
# --------------------------------------------------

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


# --------------------------------------------------
# MATERIAL HELPER WITH REUSE
# --------------------------------------------------

func make_material(color: Color) -> StandardMaterial3D:
    var material_key := color.to_html(true)

    if material_cache.has(material_key):
        return material_cache[material_key] as StandardMaterial3D

    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.9

    material_cache[material_key] = material

    return material
