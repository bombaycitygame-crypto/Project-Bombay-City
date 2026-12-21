extends Node3D

func _ready():
    create_city()

func create_city():
    # Large city ground
    make_box("City Ground", Vector3(120, 1, 120),
        Vector3(0, -0.5, 0), Color(0.35, 0.42, 0.30))

    # Main roads
    make_box("Main Road X", Vector3(120, 0.15, 12),
        Vector3(0, 0.02, 0), Color(0.12, 0.12, 0.13))

    make_box("Main Road Z", Vector3(12, 0.15, 120),
        Vector3(0, 0.03, 0), Color(0.12, 0.12, 0.13))

    # Indian residential houses
    var colors = [
        Color(0.85, 0.55, 0.35),
        Color(0.90, 0.75, 0.45),
        Color(0.65, 0.75, 0.85),
        Color(0.80, 0.65, 0.55),
        Color(0.75, 0.80, 0.55)
    ]

    for x in range(-5, 6):
        for z in range(-5, 6):
            if x == 0 or z == 0:
                continue

            var pos = Vector3(x * 10, 0, z * 10)
            var color = colors[abs(x + z) % colors.size()]

            # House walls
            make_box("Indian House", Vector3(7, 4, 7),
                pos + Vector3(0, 2, 0), color)

            # Flat rooftop
            make_box("Roof", Vector3(7.5, 0.35, 7.5),
                pos + Vector3(0, 4.15, 0),
                Color(0.35, 0.30, 0.25))

            # Front door
            make_box("Door", Vector3(1.2, 2.2, 0.15),
                pos + Vector3(0, 1.1, 3.58),
                Color(0.25, 0.12, 0.06))

            # Front windows
            make_box("Window", Vector3(1.3, 1.2, 0.15),
                pos + Vector3(-2, 2.4, 3.58),
                Color(0.25, 0.65, 0.85))

            make_box("Window", Vector3(1.3, 1.2, 0.15),
                pos + Vector3(2, 2.4, 3.58),
                Color(0.25, 0.65, 0.85))


func make_box(label, dimensions, location, color):
    var obj = MeshInstance3D.new()
    obj.name = label

    var mesh = BoxMesh.new()
    mesh.size = dimensions
    obj.mesh = mesh

    var material = StandardMaterial3D.new()
    material.albedo_color = color
    obj.material_override = material

    obj.position = location
    add_child(obj)
    
