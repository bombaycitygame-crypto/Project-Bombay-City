extends CharacterBody3D

# Danny V6: faster traversal, eased steering, slope-aware ground snapping.
# W / Up: forward; S / Down: reverse; A/D / Left/Right: steer.
# Hold Shift to sprint faster. Space: jump.

@export var walk_speed: float = 12.0
@export var run_speed: float = 24.0
@export var sprint_speed: float = 34.0
@export var turn_rate_degrees: float = 105.0
@export var acceleration: float = 44.0
@export var braking: float = 52.0
@export var jump_velocity: float = 5.2
@export var ground_probe_distance: float = 1.35

var _gravity: float = 9.8
var _character_visual: Node3D
var _gait_phase: float = 0.0
var _ground_probe: ShapeCast3D
var _last_safe_position: Vector3 = Vector3(0.0, 1.0, 0.0)
var _blocked_time: float = 0.0


func _ready() -> void:
	_character_visual = get_node_or_null("CharacterVisual") as Node3D
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	floor_snap_length = 1.5
	floor_max_angle = deg_to_rad(52.0)
	floor_stop_on_slope = false
	_ground_probe = ShapeCast3D.new()
	_ground_probe.name = "Danny_Ground_Probe"
	_ground_probe.enabled = true
	_ground_probe.target_position = Vector3(0.0, -ground_probe_distance, 0.0)
	_ground_probe.margin = 0.05
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.22
	capsule.height = 0.50
	_ground_probe.shape = capsule
	_ground_probe.position = Vector3(0.0, 0.06, 0.0)
	add_child(_ground_probe)
	print("Danny V6: walk %.1f, run %.1f, sprint %.1f m/s; smooth steering and ground assist enabled." % [walk_speed, run_speed, sprint_speed])


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	var forward_input := 0.0
	var turn_input := 0.0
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
	if absf(turn_input) > 0.001:
		rotation.y += turn_input * deg_to_rad(turn_rate_degrees) * delta

	var turning_only := absf(turn_input) > 0.001 and absf(forward_input) < 0.001
	var movement_input := forward_input
	if turning_only:
		movement_input = 0.55

	var target_speed := walk_speed
	if Input.is_key_pressed(KEY_SHIFT):
		target_speed = sprint_speed
	elif Input.is_key_pressed(KEY_CTRL):
		target_speed = run_speed
	if turning_only:
		target_speed *= 0.88

	var forward_direction := -global_transform.basis.z
	forward_direction.y = 0.0
	forward_direction = forward_direction.normalized()
	var desired_velocity := forward_direction * movement_input * target_speed
	var rate := acceleration if absf(movement_input) > 0.001 else braking
	velocity.x = move_toward(velocity.x, desired_velocity.x, rate * delta)
	velocity.z = move_toward(velocity.z, desired_velocity.z, rate * delta)

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity

	# When travelling downhill/uphill or stepping between grass and a road,
	# probe the actual collision floor so the character can snap without a jump.
	if _ground_probe != null:
		_ground_probe.force_shapecast_update()
		if _ground_probe.is_colliding() and velocity.y <= 0.0:
			var hit := _ground_probe.get_collision_point(0)
			var height_delta := hit.y - global_position.y
			if height_delta > -0.65 and height_delta < 0.28 and not is_on_floor():
				velocity.y = maxf(velocity.y, 0.0)

	var position_before_move := global_position
	move_and_slide()

	# Track a genuinely safe position only when Danny is grounded and not
	# pressing against a wall. If a building or prop traps his capsule, recover
	# to that position instead of leaving the player stuck indefinitely.
	var actual_horizontal := Vector2(
		global_position.x - position_before_move.x,
		global_position.z - position_before_move.z
	).length()
	var requested_horizontal := Vector2(velocity.x, velocity.z).length()
	if requested_horizontal > 1.0 and actual_horizontal < maxf(0.025, requested_horizontal * delta * 0.12) and is_on_wall():
		_blocked_time += delta
	else:
		_blocked_time = 0.0

	if _blocked_time >= 0.85:
		var recovery_position := _last_safe_position
		if recovery_position.distance_to(global_position) < 1.5:
			recovery_position -= forward_direction * 1.25
		global_position = recovery_position + Vector3(0.0, 0.08, 0.0)
		velocity = Vector3.ZERO
		_blocked_time = 0.0
		if _ground_probe != null:
			_ground_probe.force_shapecast_update()

	# Recover from rare collision seams so Danny cannot fall below the map.
	if is_on_floor() and global_position.y > -0.25 and not is_on_wall():
		_last_safe_position = global_position
	elif global_position.y < -2.0:
		global_position = _last_safe_position
		velocity = Vector3.ZERO
		_blocked_time = 0.0
		_ground_probe.force_shapecast_update()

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
	_gait_phase += delta * minf(horizontal_speed * 0.48, 18.0)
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
