extends CharacterBody3D

# GTA-style on-foot controls:
# - Up/Down walk forward/backward in Danny's facing direction.
# - Left/Right steer Danny while he continues walking in a smooth arc.
# - Releasing Left/Right keeps the new heading; Up then continues straight.
# - Shift runs for faster city exploration.
@export var walk_speed: float = 8.0
@export var run_speed: float = 16.0
@export var turn_rate_degrees: float = 155.0
@export var acceleration: float = 32.0
@export var braking: float = 38.0
@export var jump_velocity: float = 4.8

var _gravity: float = 9.8
var _character_visual: Node3D
var _gait_phase: float = 0.0


func _ready() -> void:
	_character_visual = get_node_or_null("CharacterVisual") as Node3D
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(48.0)
	print("Danny controls: persistent GTA-style steering, forward walking and fast sprint enabled.")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	var forward_input := 0.0
	var turn_input := 0.0

	# Keyboard arrows and WASD share the same deliberate steering model.
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W):
		forward_input += 1.0
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		forward_input -= 1.0
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		turn_input += 1.0
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		turn_input -= 1.0

	forward_input = clampf(forward_input, -1.0, 1.0)
	turn_input = clampf(turn_input, -1.0, 1.0)

	# Turning is a steering action, not sideways strafing. When the player
	# holds only Left/Right, Danny walks forward while his heading changes.
	# The new body heading is retained after the turn key is released.
	if absf(turn_input) > 0.001:
		rotation.y += turn_input * deg_to_rad(turn_rate_degrees) * delta

	var movement_input := forward_input
	var turning_only := absf(turn_input) > 0.001 and absf(forward_input) < 0.001
	if turning_only:
		movement_input = 0.72

	var forward_direction := -global_transform.basis.z
	forward_direction.y = 0.0
	forward_direction = forward_direction.normalized()

	var target_speed := run_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed
	if turning_only:
		target_speed *= 0.82

	var horizontal_direction := forward_direction * movement_input
	var target_velocity := horizontal_direction * target_speed
	var horizontal_acceleration := acceleration if absf(movement_input) > 0.001 else braking
	velocity.x = move_toward(velocity.x, target_velocity.x, horizontal_acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, horizontal_acceleration * delta)

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity

	move_and_slide()
	_animate_walk_cycle(delta)


func _animate_walk_cycle(delta: float) -> void:
	if _character_visual == null:
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if horizontal_speed < 0.25:
		for node_name in ["LeftArm", "RightArm", "LeftLeg", "RightLeg"]:
			var limb := _character_visual.get_node_or_null(node_name) as Node3D
			if limb != null:
				limb.rotation.x = move_toward(limb.rotation.x, 0.0, delta * 4.0)
		return

	_gait_phase += delta * minf(horizontal_speed * 0.9, 14.0)
	var swing := sin(_gait_phase) * 0.42
	var left_leg := _character_visual.get_node_or_null("LeftLeg") as Node3D
	var right_leg := _character_visual.get_node_or_null("RightLeg") as Node3D
	var left_arm := _character_visual.get_node_or_null("LeftArm") as Node3D
	var right_arm := _character_visual.get_node_or_null("RightArm") as Node3D
	if left_leg != null:
		left_leg.rotation.x = swing
	if right_leg != null:
		right_leg.rotation.x = -swing
	if left_arm != null:
		left_arm.rotation.x = -swing * 0.72
	if right_arm != null:
		right_arm.rotation.x = swing * 0.72
