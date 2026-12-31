extends CharacterBody3D

@export var walk_speed: float = 5.5
@export var run_speed: float = 8.5
@export var acceleration: float = 22.0
@export var jump_velocity: float = 4.8

var _gravity: float = 9.8
var _camera_pivot: Node3D
var _character_visual: Node3D
var _movement_reference_basis: Basis = Basis.IDENTITY
var _has_movement_reference: bool = false


func _ready() -> void:
	_camera_pivot = get_node_or_null("CameraPivot") as Node3D
	_character_visual = get_node_or_null("CharacterVisual") as Node3D
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	floor_snap_length = 0.35


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	var input_dir := Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
		"ui_down"
	)
	# Also support standard WASD controls while preserving the Godot arrow keys.
	var wasd := Vector2.ZERO
	if Input.is_key_pressed(KEY_A):
		wasd.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		wasd.x += 1.0
	if Input.is_key_pressed(KEY_W):
		wasd.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		wasd.y += 1.0
	if wasd.length_squared() > 0.0:
		input_dir = wasd.normalized()

	var camera_basis := global_transform.basis
	if _camera_pivot != null:
		camera_basis = _camera_pivot.global_transform.basis

	# Lock the movement reference for the duration of a key press. The camera
	# can smoothly turn behind Danny without bending his sideways movement.
	if input_dir.length_squared() > 0.001:
		if not _has_movement_reference:
			_movement_reference_basis = camera_basis
			_has_movement_reference = true
		camera_basis = _movement_reference_basis
	else:
		_has_movement_reference = false

	var forward := -camera_basis.z
	var right := camera_basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()

	var direction := (right * input_dir.x + forward * -input_dir.y).normalized()
	var target_speed := run_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed

	if direction.length_squared() > 0.001:
		velocity.x = move_toward(velocity.x, direction.x * target_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * target_speed, acceleration * delta)
		if _character_visual != null:
			var target_yaw := atan2(-direction.x, -direction.z)
			_character_visual.rotation.y = lerp_angle(_character_visual.rotation.y, target_yaw, minf(1.0, delta * 12.0))
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity

	move_and_slide()
