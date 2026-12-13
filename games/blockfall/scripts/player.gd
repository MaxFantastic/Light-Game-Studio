class_name FpsPlayer
extends CharacterBody3D
## Feet-origin first person controller. Body yaw, camera pitch, spring recoil,
## plus a sprint slide that reuses the crouch key.

signal landed(impact_speed: float)
signal footstep(speed: float)
signal slide_started
signal slide_ended

const STAND_HEIGHT := 1.80
const CROUCH_HEIGHT := 1.15
const RADIUS := 0.32
const EYE_STAND := 1.64
const EYE_CROUCH := 1.06
const EYE_SLIDE := 0.80

const WALK_SPEED := 4.4
const SPRINT_SPEED := 7.2
const CROUCH_SPEED := 2.2
const GROUND_ACCEL := 55.0
const AIR_ACCEL := 12.0
const GROUND_FRICTION := 16.0
const JUMP_VELOCITY := 6.1
const GRAVITY := 22.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12

const SLIDE_DURATION := 0.90
const SLIDE_BOOST := 1.34
const SLIDE_MIN_SPEED := 3.8
const SLIDE_DECEL := 6.5
const SLIDE_COOLDOWN := 0.85

const SPRING_STIFFNESS := 150.0
const SPRING_DAMPING := 20.0
const SHOT_RECOVERY := 21.0
const HIP_FOV := 74.0

# Stance lean (Q / E): the camera slides sideways and banks, and a short probe
# keeps the head from leaning through a wall.
const LEAN_OFFSET := 0.36
const LEAN_ROLL_DEG := 10.0
const LEAN_BLEND := 8.0

# Stamina: sprinting drains it continuously, sliding and jumping cost a chunk.
const STAMINA_MAX := 100.0
const STAMINA_SPRINT_DRAIN := 8.0
const STAMINA_REGEN := 34.0
const STAMINA_REGEN_DELAY := 0.40
const STAMINA_JUMP_COST := 6.0
const STAMINA_SLIDE_COST := 9.0
const STAMINA_MIN_TO_SPRINT := 1.0

var camera: Camera3D
var collider: CollisionShape3D
var capsule: CapsuleShape3D
var stand_probe: CapsuleShape3D
## Slightly shrunken copy of the body, used to test "am I inside geometry?".
var stuck_probe: CapsuleShape3D

## Safety net: once a character is inside a wall, move_and_slide() can only
## resolve *future* motion — it never pushes the body out — so the player stays
## frozen forever. These fields drive a periodic overlap check that lifts or
## shifts the body to the nearest verified-free spot.
const UNSTICK_INTERVAL := 0.2
var stuck_events := 0
var _unstick_timer := 0.0

## Highest ledge the controller climbs without a jump (stairs, curbs, 0.25 m
## steps). Must stay a little above the tallest stair riser used in the map.
const STEP_HEIGHT := 0.42
const STEP_SUB := 3

var sensitivity := 0.10
var input_enabled := true
var spawn_point := Vector3(0, 0.1, 10)

var move_delta := Vector2.ZERO
var crouching := false
var sprinting := false
var sliding := false
var slide_t := 0.0
var slide_cooldown := 0.0
var horizontal_speed := 0.0
## Stance lean, -1 fully left .. +1 fully right, already limited by walls.
var lean := 0.0
var stamina := STAMINA_MAX
## Set by the active weapon: 1.0 for normal kit, lower for the machine gun.
var weapon_speed_scale := 1.0

var _yaw := 0.0
var _pitch := 0.0
var _recoil := Vector2.ZERO
var _recoil_vel := Vector2.ZERO
var _shot_recoil := Vector2.ZERO
var _crouch_t := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _was_on_floor := true
var _bob_phase := 0.0
var _cam_roll := 0.0
var _step_timer := 0.0
var _slide_left := 0.0
var _slide_dir := Vector3.ZERO
var _slide_speed := 0.0
var _crouch_was_held := false
var _lean_input := 0.0
var _lean_limit := 1.0
var _stamina_hold := 0.0
var _ads_t := 0.0
var _ads_fov := 20.0
var _ads_sens := 1.0
var _ads_speed_scale := 1.0

## Camera shake: "trauma" is a 0..1 reservoir that landings, hits and
## explosions pour into. It decays on its own and the visible shake is
## trauma * trauma, so small events stay subtle and big ones hit hard.
const SHAKE_DECAY := 1.35
const SHAKE_POS := 0.085
const SHAKE_ROT := 0.042
var trauma := 0.0
var _shake_time := 0.0
var _fov_kick := 0.0
var _fov_base := HIP_FOV
var _shake_noise := FastNoiseLite.new()


func _ready() -> void:
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(46.0)
	floor_stop_on_slope = true
	collision_layer = 2
	collision_mask = 1
	add_to_group("player")

	_shake_noise.seed = 3319
	_shake_noise.frequency = 1.0
	_shake_noise.fractal_octaves = 2

	capsule = CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = STAND_HEIGHT
	stand_probe = CapsuleShape3D.new()
	stand_probe.radius = RADIUS
	stand_probe.height = STAND_HEIGHT
	stuck_probe = CapsuleShape3D.new()
	stuck_probe.radius = RADIUS * 0.90
	stuck_probe.height = CROUCH_HEIGHT

	collider = CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = STAND_HEIGHT * 0.5
	add_child(collider)

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.near = 0.03
	camera.far = 220.0
	camera.fov = HIP_FOV
	camera.current = true
	add_child(camera)


## Snaps the look direction (degrees). Used by capture scripts and cutscenes.
func set_look(yaw_deg: float, pitch_deg: float) -> void:
	_yaw = deg_to_rad(yaw_deg)
	_pitch = deg_to_rad(clampf(pitch_deg, -89.0, 89.0))
	_recoil = Vector2.ZERO
	_recoil_vel = Vector2.ZERO
	_shot_recoil = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		respawn()
		return
	if not input_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Aiming down a scope slows the look so fine adjustments stay possible.
		var sens := sensitivity * lerpf(1.0, _ads_sens, _ads_t)
		_yaw -= deg_to_rad(event.screen_relative.x * sens)
		_pitch = clampf(_pitch - deg_to_rad(event.screen_relative.y * sens), deg_to_rad(-89.0), deg_to_rad(89.0))
		move_delta += event.screen_relative


func _physics_process(delta: float) -> void:
	if not input_enabled:
		velocity.x = move_toward(velocity.x, 0.0, GROUND_FRICTION * delta)
		velocity.z = move_toward(velocity.z, 0.0, GROUND_FRICTION * delta)
		move_and_slide()
		_tick_unstick(delta)
		return

	slide_cooldown = maxf(0.0, slide_cooldown - delta)

	# Stance lean: Q peeks left, E peeks right. Both cancel out, and a probe
	# shortens the peek so the head never pokes through a wall.
	var lean_left := Input.is_action_pressed("lean_left")
	var lean_right := Input.is_action_pressed("lean_right")
	if lean_left and lean_right:
		_lean_input = 0.0
	elif lean_right:
		_lean_input = 1.0
	elif lean_left:
		_lean_input = -1.0
	else:
		_lean_input = 0.0
	_lean_limit = _lean_room(_lean_input)

	# C is both crouch and sprint-slide: tapping it at speed drops you into a slide,
	# holding it afterwards keeps the crouched pose. Edge detection is manual so
	# scripted `Input.action_press` triggers the slide the same way a key press does.
	var crouch_held := Input.is_action_pressed("crouch")
	if crouch_held and not _crouch_was_held:
		try_slide()
	_crouch_was_held = crouch_held

	var wants_crouch := Input.is_action_pressed("crouch")
	if not wants_crouch and _crouch_t > 0.01 and not can_stand():
		wants_crouch = true
	crouching = wants_crouch or sliding
	_crouch_t = move_toward(_crouch_t, 1.0 if crouching else 0.0, delta * 8.0)
	# Never grow the body into geometry. can_stand() already blocks a full
	# stand-up, but the height lerp above can still wedge the capsule halfway
	# through a ceiling lip, so each increment is tested before it is applied.
	var want_h := lerpf(STAND_HEIGHT, CROUCH_HEIGHT, _crouch_t)
	if want_h > capsule.height + 0.001 and not _free_at(global_position, want_h):
		want_h = capsule.height
		_crouch_t = clampf((STAND_HEIGHT - want_h) / (STAND_HEIGHT - CROUCH_HEIGHT), 0.0, 1.0)
	capsule.height = want_h
	collider.position.y = capsule.height * 0.5

	var move_input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	sprinting = (
		Input.is_action_pressed("sprint")
		and move_input.y < -0.15
		and _crouch_t < 0.05
		and not sliding
		and _ads_t < 0.15
		and is_on_floor()
		and stamina > STAMINA_MIN_TO_SPRINT
	)

	# Stamina: sprinting is the continuous drain, everything else is a chunk.
	if sprinting:
		stamina = maxf(0.0, stamina - STAMINA_SPRINT_DRAIN * delta)
		_stamina_hold = STAMINA_REGEN_DELAY
	elif sliding:
		_stamina_hold = STAMINA_REGEN_DELAY
	else:
		_stamina_hold = maxf(0.0, _stamina_hold - delta)
		if _stamina_hold <= 0.0:
			stamina = minf(STAMINA_MAX, stamina + STAMINA_REGEN * delta)

	if sliding:
		_slide_left -= delta
		_slide_speed = move_toward(_slide_speed, SLIDE_MIN_SPEED, SLIDE_DECEL * delta)
		velocity.x = _slide_dir.x * _slide_speed
		velocity.z = _slide_dir.z * _slide_speed
		if _slide_left <= 0.0 or not is_on_floor() or _slide_speed <= SLIDE_MIN_SPEED + 0.05:
			end_slide()
	else:
		var target_speed := WALK_SPEED
		if _crouch_t > 0.1:
			target_speed = CROUCH_SPEED
		elif sprinting:
			target_speed = SPRINT_SPEED
		# Heavy weapons drag you down: the active weapon publishes a multiplier.
		target_speed *= max_aim_move_speed() / WALK_SPEED

		var direction := global_basis * Vector3(move_input.x, 0.0, move_input.y)
		direction.y = 0.0
		if direction.length() > 1.0:
			direction = direction.normalized()

		var desired := direction * target_speed
		var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
		if direction.length() < 0.01 and is_on_floor():
			velocity.x = move_toward(velocity.x, 0.0, GROUND_FRICTION * delta * 1.6)
			velocity.z = move_toward(velocity.z, 0.0, GROUND_FRICTION * delta * 1.6)
		else:
			velocity.x = move_toward(velocity.x, desired.x, accel * delta)
			velocity.z = move_toward(velocity.z, desired.z, accel * delta)

	slide_t = move_toward(slide_t, 1.0 if sliding else 0.0, delta * 9.0)

	if is_on_floor():
		_coyote = COYOTE_TIME
	else:
		_coyote = maxf(0.0, _coyote - delta)
		velocity.y -= GRAVITY * delta

	_buffer = maxf(0.0, _buffer - delta)
	if Input.is_action_just_pressed("jump"):
		_buffer = JUMP_BUFFER
	if _buffer > 0.0 and _coyote > 0.0 and stamina >= STAMINA_JUMP_COST:
		velocity.y = JUMP_VELOCITY
		_buffer = 0.0
		_coyote = 0.0
		stamina = maxf(0.0, stamina - STAMINA_JUMP_COST)
		_stamina_hold = STAMINA_REGEN_DELAY
		end_slide()

	var fall_speed := -velocity.y
	move_and_slide()

	# A capsule-shaped character cannot climb a step on its own: the contact
	# normal on a vertical face is horizontal, so the body just stops. Lifting
	# to the lowest free height after a blocked move is what makes stairs work.
	if is_on_floor() and is_on_wall() and Vector2(velocity.x, velocity.z).length() > 0.5:
		_step_up()

	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor and fall_speed > 2.0:
		landed.emit(fall_speed)
		_recoil_vel.y += deg_to_rad(minf(fall_speed, 14.0) * 0.35)
		add_trauma(clampf(fall_speed / 18.0, 0.08, 0.42))
	_was_on_floor = on_floor

	horizontal_speed = Vector2(velocity.x, velocity.z).length()
	if global_position.y < -14.0:
		respawn()
	_tick_unstick(delta)


## Drops into a slide. Needs sprinting speed and a short cooldown between slides.
func try_slide() -> bool:
	if sliding or slide_cooldown > 0.0 or not is_on_floor():
		return false
	if not sprinting or horizontal_speed < SPRINT_SPEED * 0.85:
		return false
	if stamina < STAMINA_SLIDE_COST:
		return false
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() < 0.5:
		return false
	sliding = true
	_slide_left = SLIDE_DURATION
	_slide_dir = flat.normalized()
	_slide_speed = maxf(horizontal_speed, SPRINT_SPEED) * SLIDE_BOOST
	stamina = maxf(0.0, stamina - STAMINA_SLIDE_COST)
	_stamina_hold = STAMINA_REGEN_DELAY
	slide_started.emit()
	return true


func end_slide() -> void:
	if not sliding:
		return
	sliding = false
	_slide_left = 0.0
	slide_cooldown = SLIDE_COOLDOWN
	slide_ended.emit()


func can_slide() -> bool:
	return not sliding and slide_cooldown <= 0.0 and sprinting and is_on_floor()


func _process(delta: float) -> void:
	rotation.y = _yaw

	_recoil_vel += (-_recoil * SPRING_STIFFNESS - _recoil_vel * SPRING_DAMPING) * delta
	_recoil += _recoil_vel * delta
	_shot_recoil *= exp(-SHOT_RECOVERY * delta)

	var on_floor := is_on_floor()
	if on_floor and horizontal_speed > 0.4:
		_bob_phase += delta * horizontal_speed * 1.75
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = clampf(2.4 / maxf(horizontal_speed, 0.1), 0.26, 0.75)
			footstep.emit(horizontal_speed)

	var speed_ratio := clampf(horizontal_speed / SPRINT_SPEED, 0.0, 1.0)
	var bob := Vector3.ZERO
	if on_floor and not sliding:
		bob.y = sin(_bob_phase * 2.0) * 0.026 * speed_ratio
		bob.x = sin(_bob_phase) * 0.018 * speed_ratio

	var strafe := (global_basis.inverse() * velocity).x
	_cam_roll = lerpf(_cam_roll, clampf(-strafe * 0.006, -0.035, 0.035), 1.0 - exp(-6.0 * delta))

	var eye := lerpf(EYE_STAND, EYE_CROUCH, _crouch_t)
	# While sliding the camera drops further and pushes forward, with a banked roll.
	eye = lerpf(eye, EYE_SLIDE, slide_t)
	lean = move_toward(lean, _lean_input * _lean_limit, delta * LEAN_BLEND)
	var lean_roll := -lean * deg_to_rad(LEAN_ROLL_DEG)
	camera.position = Vector3(bob.x + lean * LEAN_OFFSET, eye + bob.y, -0.12 * slide_t)
	_apply_aim_rotation()
	camera.rotation.z = _cam_roll - deg_to_rad(6.5) * slide_t + lean_roll

	var target_fov := lerpf(HIP_FOV, _ads_fov, _ads_t) + 7.0 * slide_t * (1.0 - _ads_t)
	_fov_kick = lerpf(_fov_kick, 0.0, 1.0 - exp(-9.0 * delta))
	# The kick must NOT be folded back into the smoothed base: feeding it through
	# lerp() every frame ratchets it up (a 0.2 deg punch became a 1.5 deg pump at
	# 700 rpm, which reads as the whole picture lunging forward and back).
	_fov_base = lerpf(_fov_base, target_fov, 1.0 - exp(-8.0 * delta))
	camera.fov = _fov_base + _fov_kick

	# Shake rides on top of everything else, and is tamed while aiming down
	# sights: a scoped shot should not throw the reticle off the target.
	_shake_time += delta * (24.0 + 34.0 * trauma)
	trauma = maxf(0.0, trauma - SHAKE_DECAY * delta)
	var shake := trauma * trauma * lerpf(1.0, 0.30, _ads_t)
	if shake > 0.0001:
		var nx := _shake_noise.get_noise_2d(_shake_time, 11.0)
		var ny := _shake_noise.get_noise_2d(_shake_time, 47.0)
		var nr := _shake_noise.get_noise_2d(_shake_time, 83.0)
		camera.position.x += nx * SHAKE_POS * shake
		camera.position.y += ny * SHAKE_POS * shake
		camera.rotation.z += nr * SHAKE_ROT * 1.7 * shake


func _apply_aim_rotation() -> void:
	camera.rotation.x = clampf(_pitch + _recoil.x + _shot_recoil.x, deg_to_rad(-89.0), deg_to_rad(89.0))
	camera.rotation.y = _recoil.y + _shot_recoil.y


## Mouse aim and ballistic recoil, independent of the animation's camera kick.
func shot_basis(recoil_degrees: Vector2) -> Basis:
	var pitch := clampf(_pitch + deg_to_rad(recoil_degrees.x), deg_to_rad(-89.0), deg_to_rad(89.0))
	var yaw := _yaw - deg_to_rad(recoil_degrees.y)
	return Basis.from_euler(Vector3(pitch, yaw, 0.0))


## Aim-down-sights blend, driven by the weapon (0 = hipfire, 1 = fully scoped).
func set_ads(amount: float, fov: float, sens_scale: float, speed_scale: float) -> void:
	_ads_t = clampf(amount, 0.0, 1.0)
	if fov > 0.0:
		_ads_fov = clampf(fov, 6.0, HIP_FOV)
	_ads_sens = clampf(sens_scale, 0.05, 1.0)
	_ads_speed_scale = speed_scale


func ads_amount() -> float:
	return _ads_t


func max_aim_move_speed() -> float:
	return WALK_SPEED * weapon_speed_scale * lerpf(1.0, _ads_speed_scale, _ads_t)


## Feed the camera-shake reservoir for landings and close explosions.
func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


## Current visible shake strength (trauma squared, 0..1).
func shake_amount() -> float:
	return trauma * trauma


## A short outward FOV kick, in degrees — the "punch" of a shot. It is a *peak*
## that decays, never a sum: accumulating it during full auto turns the picture
## into a zoom pump (the "forward/back lurching" you feel when spraying).
func punch_fov(degrees: float) -> void:
	_fov_kick = maxf(_fov_kick, clampf(degrees, 0.0, 2.5))


func add_recoil(pitch_deg: float, yaw_deg: float) -> void:
	_recoil_vel.x += deg_to_rad(pitch_deg)
	_recoil_vel.y += deg_to_rad(yaw_deg)


func kick_shot(pitch_deg: float, yaw_deg: float) -> void:
	var scale := lerpf(1.0, 0.45, _ads_t)
	_shot_recoil += Vector2(deg_to_rad(pitch_deg), deg_to_rad(yaw_deg)) * scale
	_shot_recoil.x = minf(_shot_recoil.x, deg_to_rad(3.0))
	_apply_aim_rotation()


## How far the head may travel sideways: 1.0 when clear, less next to a wall.
func _lean_room(dir: float) -> float:
	if absf(dir) < 0.01:
		return 1.0
	var eye := lerpf(EYE_STAND, EYE_CROUCH, _crouch_t)
	var from := global_position + Vector3.UP * eye
	var side := global_basis.x.normalized() * dir
	var to := from + side * (LEAN_OFFSET + RADIUS)
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return 1.0
	var dist := from.distance_to(hit["position"])
	return clampf((dist - RADIUS * 0.55) / LEAN_OFFSET, 0.0, 1.0)


func lean_amount() -> float:
	return lean


func stamina_ratio() -> float:
	return clampf(stamina / STAMINA_MAX, 0.0, 1.0)


## Lifts the body to the lowest position within STEP_HEIGHT where the capsule is
## free, so the next frame's horizontal motion carries it onto the step.
func _step_up() -> void:
	var base := global_position
	var slice := STEP_HEIGHT / float(STEP_SUB)
	for i in STEP_SUB:
		var lifted := base + Vector3.UP * (slice * float(i + 1))
		if _free_at(lifted, capsule.height):
			global_position = lifted
			if velocity.y < 0.0:
				velocity.y = 0.0
			return


func can_stand() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = stand_probe
	query.transform = Transform3D(global_basis, global_position + Vector3.UP * (STAND_HEIGHT * 0.5 + 0.02))
	query.exclude = [get_rid()]
	query.collision_mask = 1
	query.margin = 0.005
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## True when a body of `height` could stand at `pos` without touching the world.
## The probe is a little smaller than the real capsule so that resting on the
## floor (floor snapping always overlaps a hair) does not count as "stuck".
func _free_at(pos: Vector3, height: float) -> bool:
	stuck_probe.height = maxf(height - RADIUS * 0.24, RADIUS * 2.0 + 0.01)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = stuck_probe
	query.transform = Transform3D(global_basis, pos + Vector3.UP * (height * 0.5))
	query.exclude = [get_rid()]
	query.collision_mask = 1
	query.margin = 0.0
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Public so tests and tools can force a check.
func is_stuck() -> bool:
	return not _free_at(global_position, capsule.height)


func unstuck() -> bool:
	var height := capsule.height
	if _free_at(global_position, height):
		return false
	# 1) Lift a little: most wedges are a foot caught under a lip or in a gap.
	for up: float in [0.06, 0.12, 0.20, 0.32, 0.48, 0.70, 1.00]:
		var lifted := global_position + Vector3.UP * up
		if _free_at(lifted, height):
			_settle_to(lifted)
			return true
	# 2) Step sideways to the closest free ring position.
	for radius: float in [0.18, 0.32, 0.50, 0.75, 1.05, 1.40]:
		for i in 16:
			var angle := TAU * float(i) / 16.0
			var flat := global_position + Vector3(cos(angle) * radius, 0.05, sin(angle) * radius)
			if _free_at(flat, height):
				_settle_to(flat)
				return true
	# 3) Give up and put the player back at the spawn point.
	respawn()
	return true


func _settle_to(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func _tick_unstick(delta: float) -> void:
	_unstick_timer -= delta
	if _unstick_timer > 0.0:
		return
	_unstick_timer = UNSTICK_INTERVAL
	# Only when actually inside something: a free body costs one shape query.
	if is_stuck() and unstuck():
		stuck_events += 1


func consume_look_delta() -> Vector2:
	var d := move_delta
	move_delta = Vector2.ZERO
	return d


func respawn() -> void:
	global_position = spawn_point
	velocity = Vector3.ZERO
	_yaw = 0.0
	_pitch = 0.0
	_recoil = Vector2.ZERO
	_recoil_vel = Vector2.ZERO
	_shot_recoil = Vector2.ZERO
	_crouch_t = 0.0
	_coyote = 0.0
	_buffer = 0.0
	horizontal_speed = 0.0
	sliding = false
	slide_t = 0.0
	_slide_left = 0.0
	slide_cooldown = 0.0
	lean = 0.0
	_lean_input = 0.0
	_lean_limit = 1.0
	stamina = STAMINA_MAX
	_stamina_hold = 0.0
	reset_physics_interpolation()


func state_label() -> String:
	if sliding:
		return "SLIDE"
	if not is_on_floor():
		return "AIR"
	if absf(lean) > 0.35:
		return "LEAN-L" if lean < 0.0 else "LEAN-R"
	if crouching:
		return "CROUCH"
	if sprinting:
		return "SPRINT"
	if horizontal_speed > 0.25:
		return "WALK"
	return "IDLE"
