
extends CharacterBody3D

@export var speed: float = 5.0
@export var jump_velocity: float = 4.5
@export var rotation_speed: float = 10.0

var gravity: float = 9.8
@onready var camera_pivot: Node3D = $CameraPivot

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta

    var input_dir := Input.get_vector(
        "ui_left", "ui_right",
        "ui_up", "ui_down"
    )

    var camera_basis := camera_pivot.global_transform.basis
    var direction := camera_basis * Vector3(
        input_dir.x, 0.0, input_dir.y
    )
    direction.y = 0.0
    direction = direction.normalized()

    velocity.x = direction.x * speed
    velocity.z = direction.z * speed

    if direction.length() > 0.01:
        var target_angle := atan2(-direction.x, -direction.z)
        rotation.y = lerp_angle(
            rotation.y, target_angle, rotation_speed * delta
        )

    if Input.is_action_just_pressed("ui_accept") and is_on_floor():
        velocity.y = jump_velocity

    move_and_slide()
    
